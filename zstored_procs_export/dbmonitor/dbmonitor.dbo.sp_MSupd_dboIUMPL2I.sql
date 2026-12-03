-- Database: dbmonitor
-- Schema: dbo
-- Procedure: sp_MSupd_dboIUMPL2I

create procedure [sp_MSupd_dboIUMPL2I]
  @c1 varchar(16) = NULL,
  @c2 varchar(3) = NULL,
  @c3 varchar(5) = NULL,
  @c4 varchar(2) = NULL,
  @c5 varchar(2) = NULL,
  @c6 varchar(2) = NULL,
  @c7 varchar(30) = NULL,
  @c8 numeric(6,0) = NULL,
  @c9 numeric(6,0) = NULL,
  @c10 varchar(4) = NULL,
  @c11 varchar(2) = NULL,
  @c12 varchar(4) = NULL,
  @c13 varchar(70) = NULL,
  @c14 varchar(4) = NULL,
  @c15 varchar(8) = NULL,
  @c16 varchar(4) = NULL,
  @c17 varchar(30) = NULL,
  @c18 numeric(5,2) = NULL,
  @c19 varchar(1) = NULL,
  @c20 varchar(2) = NULL,
  @c21 varchar(20) = NULL,
  @c22 varchar(10) = NULL,
  @c23 varchar(10) = NULL,
  @c24 varchar(10) = NULL,
  @c25 varchar(60) = NULL,
  @c26 varchar(60) = NULL,
  @c27 varchar(60) = NULL,
  @c28 varchar(6) = NULL,
  @c29 varchar(20) = NULL,
  @c30 varchar(6) = NULL,
  @c31 numeric(21,6) = NULL,
  @c32 numeric(21,6) = NULL,
  @c33 numeric(21,6) = NULL,
  @c34 numeric(21,6) = NULL,
  @c35 numeric(21,6) = NULL,
  @c36 numeric(21,6) = NULL,
  @c37 numeric(21,6) = NULL,
  @c38 numeric(21,6) = NULL,
  @c39 numeric(21,6) = NULL,
  @c40 numeric(21,6) = NULL,
  @c41 numeric(21,6) = NULL,
  @c42 numeric(21,6) = NULL,
  @c43 numeric(21,6) = NULL,
  @c44 numeric(21,6) = NULL,
  @c45 numeric(21,6) = NULL,
  @c46 numeric(21,6) = NULL,
  @c47 numeric(21,6) = NULL,
  @c48 numeric(11,8) = NULL,
  @c49 varchar(100) = NULL,
  @c50 numeric(2,0) = NULL,
  @c51 numeric(2,0) = NULL,
  @c52 varchar(4) = NULL,
  @c53 varchar(30) = NULL,
  @c54 numeric(11,8) = NULL,
  @c55 numeric(11,8) = NULL,
  @c56 varchar(12) = NULL,
  @c57 varchar(40) = NULL,
  @c58 varchar(8) = NULL,
  @c59 numeric(5,2) = NULL,
  @c60 varchar(8) = NULL,
  @c61 numeric(21,6) = NULL,
  @c62 numeric(21,6) = NULL,
  @c63 numeric(21,6) = NULL,
  @c64 numeric(21,6) = NULL,
  @c65 varchar(10) = NULL,
  @c66 varchar(10) = NULL,
  @c67 varchar(1) = NULL,
  @c68 numeric(10,0) = NULL,
  @c69 numeric(21,6) = NULL,
  @c70 numeric(21,6) = NULL,
  @c71 numeric(21,6) = NULL,
  @c72 numeric(21,6) = NULL,
  @c73 numeric(21,6) = NULL,
  @c74 numeric(21,6) = NULL,
  @c75 numeric(21,6) = NULL,
  @c76 numeric(14,2) = NULL,
  @c77 varchar(1) = NULL,
  @c78 varchar(4) = NULL,
  @c79 varchar(3) = NULL,
  @c80 varchar(1) = NULL,
  @c81 varchar(1) = NULL,
  @c82 varchar(1) = NULL,
  @c83 varchar(1) = NULL,
  @c84 numeric(4,0) = NULL,
  @c85 varchar(12) = NULL,
  @c86 varchar(30) = NULL,
  @c87 varchar(4) = NULL,
  @c88 varchar(4) = NULL,
  @c89 varchar(10) = NULL,
  @c90 varchar(4) = NULL,
  @c91 numeric(1,0) = NULL,
  @c92 numeric(1,0) = NULL,
  @c93 varchar(1) = NULL,
  @c94 numeric(17,2) = NULL,
  @c95 numeric(7,4) = NULL,
  @c96 varchar(1) = NULL,
  @c97 varchar(1) = NULL,
  @c98 varchar(1) = NULL,
  @c99 varchar(1) = NULL,
  @c100 varchar(1) = NULL,
  @c101 varchar(1) = NULL,
  @c102 varchar(1) = NULL,
  @c103 varchar(1) = NULL,
  @c104 varchar(1) = NULL,
  @c105 numeric(1,0) = NULL,
  @c106 varchar(4) = NULL,
  @c107 numeric(12,6) = NULL,
  @c108 varchar(4) = NULL,
  @c109 numeric(12,6) = NULL,
  @c110 numeric(21,6) = NULL,
  @c111 numeric(21,6) = NULL,
  @c112 numeric(21,6) = NULL,
  @c113 numeric(21,6) = NULL,
  @c114 numeric(21,6) = NULL,
  @c115 numeric(21,6) = NULL,
  @c116 numeric(21,6) = NULL,
  @c117 numeric(21,6) = NULL,
  @c118 numeric(21,6) = NULL,
  @c119 numeric(21,6) = NULL,
  @c120 numeric(21,6) = NULL,
  @c121 numeric(21,6) = NULL,
  @c122 numeric(21,6) = NULL,
  @c123 numeric(21,6) = NULL,
  @c124 numeric(21,6) = NULL,
  @c125 numeric(21,6) = NULL,
  @c126 numeric(21,6) = NULL,
  @c127 numeric(21,6) = NULL,
  @c128 numeric(21,6) = NULL,
  @c129 numeric(21,6) = NULL,
  @c130 numeric(21,6) = NULL,
  @c131 numeric(21,6) = NULL,
  @c132 numeric(21,6) = NULL,
  @c133 numeric(21,6) = NULL,
  @c134 numeric(21,6) = NULL,
  @c135 numeric(21,6) = NULL,
  @c136 varchar(30) = NULL,
  @c137 varchar(6) = NULL,
  @pkc1 varchar(16) = NULL,
  @pkc2 varchar(3) = NULL,
  @pkc3 varchar(5) = NULL,
  @pkc4 varchar(2) = NULL,
  @bitmap binary(18)  as  begin  
 declare @primarykey_text nvarchar(100) = ''
if (substring(@bitmap,1,1) & 1 = 1) or   (substring(@bitmap,1,1) & 2 = 2) or   (substring(@bitmap,1,1) & 4 = 4) or   (substring(@bitmap,1,1) & 8 = 8)  begin 
update [FGEN_SG].[IUMPL2I] set
  [IUWP2_POL_NO] = case substring(@bitmap,1,1) & 1 when 1 then @c1 else [IUWP2_POL_NO] end,
  [IUWP2_POL_ENDT_NO] = case substring(@bitmap,1,1) & 2 when 2 then @c2 else [IUWP2_POL_ENDT_NO] end,
  [IUWP2_ITEM_NO] = case substring(@bitmap,1,1) & 4 when 4 then @c3 else [IUWP2_ITEM_NO] end,
  [IUWP2_SECT_NO] = case substring(@bitmap,1,1) & 8 when 8 then @c4 else [IUWP2_SECT_NO] end,
  [IUWP2_ITEM_ST] = case substring(@bitmap,1,1) & 16 when 16 then @c5 else [IUWP2_ITEM_ST] end,
  [IUWP2_ENDT_CD] = case substring(@bitmap,1,1) & 32 when 32 then @c6 else [IUWP2_ENDT_CD] end,
  [IUWP2_ENDT_DC] = case substring(@bitmap,1,1) & 64 when 64 then @c7 else [IUWP2_ENDT_DC] end,
  [IUWP2_ITEM_EFF_DT] = case substring(@bitmap,1,1) & 128 when 128 then @c8 else [IUWP2_ITEM_EFF_DT] end,
  [IUWP2_ITEM_TO_DT] = case substring(@bitmap,2,1) & 1 when 1 then @c9 else [IUWP2_ITEM_TO_DT] end,
  [IUWP2_SECT_CL] = case substring(@bitmap,2,1) & 2 when 2 then @c10 else [IUWP2_SECT_CL] end,
  [IUWP2_TERM] = case substring(@bitmap,2,1) & 4 when 4 then @c11 else [IUWP2_TERM] end,
  [IUWP2_INT_CD] = case substring(@bitmap,2,1) & 8 when 8 then @c12 else [IUWP2_INT_CD] end,
  [IUWP2_INT_DC] = case substring(@bitmap,2,1) & 16 when 16 then @c13 else [IUWP2_INT_DC] end,
  [IUWP2_BAS_RT] = case substring(@bitmap,2,1) & 32 when 32 then @c14 else [IUWP2_BAS_RT] end,
  [IUWP2_POST_CD] = case substring(@bitmap,2,1) & 64 when 64 then @c15 else [IUWP2_POST_CD] end,
  [IUWP2_RSK_CAT] = case substring(@bitmap,2,1) & 128 when 128 then @c16 else [IUWP2_RSK_CAT] end,
  [IUWP2_RSK_BLK_CD] = case substring(@bitmap,3,1) & 1 when 1 then @c17 else [IUWP2_RSK_BLK_CD] end,
  [IUWP2_EML] = case substring(@bitmap,3,1) & 2 when 2 then @c18 else [IUWP2_EML] end,
  [IUWP2_CL_SCR_CD] = case substring(@bitmap,3,1) & 4 when 4 then @c19 else [IUWP2_CL_SCR_CD] end,
  [IUWP2_DEDUCT_TP] = case substring(@bitmap,3,1) & 8 when 8 then @c20 else [IUWP2_DEDUCT_TP] end,
  [IUWP2_DEDUCT] = case substring(@bitmap,3,1) & 16 when 16 then @c21 else [IUWP2_DEDUCT] end,
  [IUWP2_PROMPT1] = case substring(@bitmap,3,1) & 32 when 32 then @c22 else [IUWP2_PROMPT1] end,
  [IUWP2_PROMPT2] = case substring(@bitmap,3,1) & 64 when 64 then @c23 else [IUWP2_PROMPT2] end,
  [IUWP2_PROMPT3] = case substring(@bitmap,3,1) & 128 when 128 then @c24 else [IUWP2_PROMPT3] end,
  [IUWP2_DESC1] = case substring(@bitmap,4,1) & 1 when 1 then @c25 else [IUWP2_DESC1] end,
  [IUWP2_DESC2] = case substring(@bitmap,4,1) & 2 when 2 then @c26 else [IUWP2_DESC2] end,
  [IUWP2_DESC3] = case substring(@bitmap,4,1) & 4 when 4 then @c27 else [IUWP2_DESC3] end,
  [IUWP2_MAP_REF_NO] = case substring(@bitmap,4,1) & 8 when 8 then @c28 else [IUWP2_MAP_REF_NO] end,
  [IUWP2_DECLARATION_NO] = case substring(@bitmap,4,1) & 16 when 16 then @c29 else [IUWP2_DECLARATION_NO] end,
  [IUWP2_DECL_FOR] = case substring(@bitmap,4,1) & 32 when 32 then @c30 else [IUWP2_DECL_FOR] end,
  [IUWP2_INCR_SI] = case substring(@bitmap,4,1) & 64 when 64 then @c31 else [IUWP2_INCR_SI] end,
  [IUWP2_INCR_ADMIN_EXP] = case substring(@bitmap,4,1) & 128 when 128 then @c32 else [IUWP2_INCR_ADMIN_EXP] end,
  [IUWP2_INCR_ACT_PREM] = case substring(@bitmap,5,1) & 1 when 1 then @c33 else [IUWP2_INCR_ACT_PREM] end,
  [IUWP2_INCR_LIMIT] = case substring(@bitmap,5,1) & 2 when 2 then @c34 else [IUWP2_INCR_LIMIT] end,
  [IUWP2_INCR_UW_GPREM] = case substring(@bitmap,5,1) & 4 when 4 then @c35 else [IUWP2_INCR_UW_GPREM] end,
  [IUWP2_INCR_UW_NPREM] = case substring(@bitmap,5,1) & 8 when 8 then @c36 else [IUWP2_INCR_UW_NPREM] end,
  [IUWP2_INCR_AC_GPREM] = case substring(@bitmap,5,1) & 16 when 16 then @c37 else [IUWP2_INCR_AC_GPREM] end,
  [IUWP2_INCR_AC_NPREM] = case substring(@bitmap,5,1) & 32 when 32 then @c38 else [IUWP2_INCR_AC_NPREM] end,
  [IUWP2_OWN_INCR_SI] = case substring(@bitmap,5,1) & 64 when 64 then @c39 else [IUWP2_OWN_INCR_SI] end,
  [IUWP2_OWN_INCR_ADMIN_EXP] = case substring(@bitmap,5,1) & 128 when 128 then @c40 else [IUWP2_OWN_INCR_ADMIN_EXP] end,
  [IUWP2_OWN_INCR_ACT_PREM] = case substring(@bitmap,6,1) & 1 when 1 then @c41 else [IUWP2_OWN_INCR_ACT_PREM] end,
  [IUWP2_OWN_INCR_LIMIT] = case substring(@bitmap,6,1) & 2 when 2 then @c42 else [IUWP2_OWN_INCR_LIMIT] end,
  [IUWP2_OWN_INCR_UW_GPREM] = case substring(@bitmap,6,1) & 4 when 4 then @c43 else [IUWP2_OWN_INCR_UW_GPREM] end,
  [IUWP2_OWN_INCR_UW_NPREM] = case substring(@bitmap,6,1) & 8 when 8 then @c44 else [IUWP2_OWN_INCR_UW_NPREM] end,
  [IUWP2_OWN_INCR_AC_GPREM] = case substring(@bitmap,6,1) & 16 when 16 then @c45 else [IUWP2_OWN_INCR_AC_GPREM] end,
  [IUWP2_OWN_INCR_AC_NPREM] = case substring(@bitmap,6,1) & 32 when 32 then @c46 else [IUWP2_OWN_INCR_AC_NPREM] end,
  [IUWP2_RI_RETN] = case substring(@bitmap,6,1) & 64 when 64 then @c47 else [IUWP2_RI_RETN] end,
  [IUWP2_RETN_PER] = case substring(@bitmap,6,1) & 128 when 128 then @c48 else [IUWP2_RETN_PER] end,
  [IUWP2_WAR] = case substring(@bitmap,7,1) & 1 when 1 then @c49 else [IUWP2_WAR] end,
  [IUWP2_LAST_COVG_SEQ] = case substring(@bitmap,7,1) & 2 when 2 then @c50 else [IUWP2_LAST_COVG_SEQ] end,
  [IUWP2_MAX_SECT_NO] = case substring(@bitmap,7,1) & 4 when 4 then @c51 else [IUWP2_MAX_SECT_NO] end,
  [IUWP2_COVER_CD] = case substring(@bitmap,7,1) & 8 when 8 then @c52 else [IUWP2_COVER_CD] end,
  [IUWP2_COVER_CD_DC] = case substring(@bitmap,7,1) & 16 when 16 then @c53 else [IUWP2_COVER_CD_DC] end,
  [IUWP2_SH_TERM_LOADX] = case substring(@bitmap,7,1) & 32 when 32 then @c54 else [IUWP2_SH_TERM_LOADX] end,
  [IUWP2_SH_TERM_CANX] = case substring(@bitmap,7,1) & 64 when 64 then @c55 else [IUWP2_SH_TERM_CANX] end,
  [IUWP2_OTH_INT_PTY_CD] = case substring(@bitmap,7,1) & 128 when 128 then @c56 else [IUWP2_OTH_INT_PTY_CD] end,
  [IUWP2_OTH_INT_PTY] = case substring(@bitmap,8,1) & 1 when 1 then @c57 else [IUWP2_OTH_INT_PTY] end,
  [IUWP2_CATAST_CD] = case substring(@bitmap,8,1) & 2 when 2 then @c58 else [IUWP2_CATAST_CD] end,
  [IUWP2_EMLX] = case substring(@bitmap,8,1) & 4 when 4 then @c59 else [IUWP2_EMLX] end,
  [IUWP2_STAT_CD] = case substring(@bitmap,8,1) & 8 when 8 then @c60 else [IUWP2_STAT_CD] end,
  [IUWP2_NEW_PREM] = case substring(@bitmap,8,1) & 16 when 16 then @c61 else [IUWP2_NEW_PREM] end,
  [IUWP2_OWN_NEW_PREM] = case substring(@bitmap,8,1) & 32 when 32 then @c62 else [IUWP2_OWN_NEW_PREM] end,
  [IUWP2_CUM_SI] = case substring(@bitmap,8,1) & 64 when 64 then @c63 else [IUWP2_CUM_SI] end,
  [IUWP2_OWN_CUM_SI] = case substring(@bitmap,8,1) & 128 when 128 then @c64 else [IUWP2_OWN_CUM_SI] end,
  [ZS_TDAV1] = case substring(@bitmap,9,1) & 1 when 1 then @c65 else [ZS_TDAV1] end,
  [ZS_TDAV2] = case substring(@bitmap,9,1) & 2 when 2 then @c66 else [ZS_TDAV2] end,
  [IUWP2_SERV_ID] = case substring(@bitmap,9,1) & 4 when 4 then @c67 else [IUWP2_SERV_ID] end,
  [IUWP2_ITEM_SYN_KEY] = case substring(@bitmap,9,1) & 8 when 8 then @c68 else [IUWP2_ITEM_SYN_KEY] end,
  [IUWP2_UPR_AMT_OC] = case substring(@bitmap,9,1) & 16 when 16 then @c69 else [IUWP2_UPR_AMT_OC] end,
  [IUWP2_UPR_AMT_BASE] = case substring(@bitmap,9,1) & 32 when 32 then @c70 else [IUWP2_UPR_AMT_BASE] end,
  [IUWP2_EPR_AMT_OC] = case substring(@bitmap,9,1) & 64 when 64 then @c71 else [IUWP2_EPR_AMT_OC] end,
  [IUWP2_EPR_AMT_BASE] = case substring(@bitmap,9,1) & 128 when 128 then @c72 else [IUWP2_EPR_AMT_BASE] end,
  [IUWP2_DED_UPR_AMT_OC] = case substring(@bitmap,10,1) & 1 when 1 then @c73 else [IUWP2_DED_UPR_AMT_OC] end,
  [IUWP2_DED_UPR_AMT_BASE] = case substring(@bitmap,10,1) & 2 when 2 then @c74 else [IUWP2_DED_UPR_AMT_BASE] end,
  [IUWP2_DED_EPR_AMT_OC] = case substring(@bitmap,10,1) & 4 when 4 then @c75 else [IUWP2_DED_EPR_AMT_OC] end,
  [IUWP2_DED_EPR_AMT_BASE] = case substring(@bitmap,10,1) & 8 when 8 then @c76 else [IUWP2_DED_EPR_AMT_BASE] end,
  [IUWP2_UNLIMIT_SI] = case substring(@bitmap,10,1) & 16 when 16 then @c77 else [IUWP2_UNLIMIT_SI] end,
  [IUWP2_DED_CODE] = case substring(@bitmap,10,1) & 32 when 32 then @c78 else [IUWP2_DED_CODE] end,
  [IUWP2_PLAN_NO] = case substring(@bitmap,10,1) & 64 when 64 then @c79 else [IUWP2_PLAN_NO] end,
  [IUWP2_OWN_CHG_FLG] = case substring(@bitmap,10,1) & 128 when 128 then @c80 else [IUWP2_OWN_CHG_FLG] end,
  [IUWP2_CAR_CHG_FLG] = case substring(@bitmap,11,1) & 1 when 1 then @c81 else [IUWP2_CAR_CHG_FLG] end,
  [IUWP2_NCD_TRANSF] = case substring(@bitmap,11,1) & 2 when 2 then @c82 else [IUWP2_NCD_TRANSF] end,
  [IUWP2_PRORATA_BASIS] = case substring(@bitmap,11,1) & 4 when 4 then @c83 else [IUWP2_PRORATA_BASIS] end,
  [IUWP2_LAST_LOAD_REC] = case substring(@bitmap,11,1) & 8 when 8 then @c84 else [IUWP2_LAST_LOAD_REC] end,
  [IUWP2_INS_CD] = case substring(@bitmap,11,1) & 16 when 16 then @c85 else [IUWP2_INS_CD] end,
  [IUWP2_INS_NM] = case substring(@bitmap,11,1) & 32 when 32 then @c86 else [IUWP2_INS_NM] end,
  [IUWP2_ENDT_REAS] = case substring(@bitmap,11,1) & 64 when 64 then @c87 else [IUWP2_ENDT_REAS] end,
  [IUWP2_TERR_CD] = case substring(@bitmap,11,1) & 128 when 128 then @c88 else [IUWP2_TERR_CD] end,
  [IUWP2_ZIP_CD] = case substring(@bitmap,12,1) & 1 when 1 then @c89 else [IUWP2_ZIP_CD] end,
  [IUWP2_CON_CD] = case substring(@bitmap,12,1) & 2 when 2 then @c90 else [IUWP2_CON_CD] end,
  [IUWP2_UNIT] = case substring(@bitmap,12,1) & 4 when 4 then @c91 else [IUWP2_UNIT] end,
  [IUWP2_LOP] = case substring(@bitmap,12,1) & 8 when 8 then @c92 else [IUWP2_LOP] end,
  [IUWP2_SI_TP] = case substring(@bitmap,12,1) & 16 when 16 then @c93 else [IUWP2_SI_TP] end,
  [IUWP2_AGREE_VAL] = case substring(@bitmap,12,1) & 32 when 32 then @c94 else [IUWP2_AGREE_VAL] end,
  [IUWP2_SELF_INS_PER] = case substring(@bitmap,12,1) & 64 when 64 then @c95 else [IUWP2_SELF_INS_PER] end,
  [IUWP2_AD_REFUND_FLG] = case substring(@bitmap,12,1) & 128 when 128 then @c96 else [IUWP2_AD_REFUND_FLG] end,
  [IUWP2_FLAG1] = case substring(@bitmap,13,1) & 1 when 1 then @c97 else [IUWP2_FLAG1] end,
  [IUWP2_FLAG2] = case substring(@bitmap,13,1) & 2 when 2 then @c98 else [IUWP2_FLAG2] end,
  [IUWP2_FLAG3] = case substring(@bitmap,13,1) & 4 when 4 then @c99 else [IUWP2_FLAG3] end,
  [IUWP2_FLAG4] = case substring(@bitmap,13,1) & 8 when 8 then @c100 else [IUWP2_FLAG4] end,
  [IUWP2_FLAG5] = case substring(@bitmap,13,1) & 16 when 16 then @c101 else [IUWP2_FLAG5] end,
  [IUWP2_FLAG6] = case substring(@bitmap,13,1) & 32 when 32 then @c102 else [IUWP2_FLAG6] end,
  [IUWP2_FLAG7] = case substring(@bitmap,13,1) & 64 when 64 then @c103 else [IUWP2_FLAG7] end,
  [IUWP2_FLAG8] = case substring(@bitmap,13,1) & 128 when 128 then @c104 else [IUWP2_FLAG8] end,
  [CLASS_CODE] = case substring(@bitmap,14,1) & 1 when 1 then @c105 else [CLASS_CODE] end,
  [IUWP2_PREM_CURR] = case substring(@bitmap,14,1) & 2 when 2 then @c106 else [IUWP2_PREM_CURR] end,
  [IUWP2_PREM_CURR_RATE] = case substring(@bitmap,14,1) & 4 when 4 then @c107 else [IUWP2_PREM_CURR_RATE] end,
  [IUWP2_SI_CURR] = case substring(@bitmap,14,1) & 8 when 8 then @c108 else [IUWP2_SI_CURR] end,
  [IUWP2_SI_CURR_RATE] = case substring(@bitmap,14,1) & 16 when 16 then @c109 else [IUWP2_SI_CURR_RATE] end,
  [IUWP2_INCR_SI_BASE] = case substring(@bitmap,14,1) & 32 when 32 then @c110 else [IUWP2_INCR_SI_BASE] end,
  [IUWP2_OWN_INCR_SI_BASE] = case substring(@bitmap,14,1) & 64 when 64 then @c111 else [IUWP2_OWN_INCR_SI_BASE] end,
  [IUWP2_CUM_SI_BASE] = case substring(@bitmap,14,1) & 128 when 128 then @c112 else [IUWP2_CUM_SI_BASE] end,
  [IUWP2_OWN_CUM_SI_BASE] = case substring(@bitmap,15,1) & 1 when 1 then @c113 else [IUWP2_OWN_CUM_SI_BASE] end,
  [IUWP2_INCR_ACT_PREM_BASE] = case substring(@bitmap,15,1) & 2 when 2 then @c114 else [IUWP2_INCR_ACT_PREM_BASE] end,
  [IUWP2_INCR_UW_GPREM_BASE] = case substring(@bitmap,15,1) & 4 when 4 then @c115 else [IUWP2_INCR_UW_GPREM_BASE] end,
  [IUWP2_INCR_UW_NPREM_BASE] = case substring(@bitmap,15,1) & 8 when 8 then @c116 else [IUWP2_INCR_UW_NPREM_BASE] end,
  [IUWP2_INCR_AC_GPREM_BASE] = case substring(@bitmap,15,1) & 16 when 16 then @c117 else [IUWP2_INCR_AC_GPREM_BASE] end,
  [IUWP2_INCR_AC_NPREM_BASE] = case substring(@bitmap,15,1) & 32 when 32 then @c118 else [IUWP2_INCR_AC_NPREM_BASE] end,
  [IUWP2_OWN_INCR_ACT_PREM_BASE] = case substring(@bitmap,15,1) & 64 when 64 then @c119 else [IUWP2_OWN_INCR_ACT_PREM_BASE] end,
  [IUWP2_OWN_INCR_UW_GPREM_BASE] = case substring(@bitmap,15,1) & 128 when 128 then @c120 else [IUWP2_OWN_INCR_UW_GPREM_BASE] end,
  [IUWP2_OWN_INCR_UW_NPREM_BASE] = case substring(@bitmap,16,1) & 1 when 1 then @c121 else [IUWP2_OWN_INCR_UW_NPREM_BASE] end,
  [IUWP2_OWN_INCR_AC_GPREM_BASE] = case substring(@bitmap,16,1) & 2 when 2 then @c122 else [IUWP2_OWN_INCR_AC_GPREM_BASE] end,
  [IUWP2_OWN_INCR_AC_NPREM_BASE] = case substring(@bitmap,16,1) & 4 when 4 then @c123 else [IUWP2_OWN_INCR_AC_NPREM_BASE] end,
  [IUWP2_NEW_PREM_BASE] = case substring(@bitmap,16,1) & 8 when 8 then @c124 else [IUWP2_NEW_PREM_BASE] end,
  [IUWP2_OWN_NEW_PREM_BASE] = case substring(@bitmap,16,1) & 16 when 16 then @c125 else [IUWP2_OWN_NEW_PREM_BASE] end,
  [IUWP2_INCR_ADMIN_EXP_BASE] = case substring(@bitmap,16,1) & 32 when 32 then @c126 else [IUWP2_INCR_ADMIN_EXP_BASE] end,
  [IUWP2_INCR_LIMIT_BASE] = case substring(@bitmap,16,1) & 64 when 64 then @c127 else [IUWP2_INCR_LIMIT_BASE] end,
  [IUWP2_OWN_INCR_ADMIN_EXP_BASE] = case substring(@bitmap,16,1) & 128 when 128 then @c128 else [IUWP2_OWN_INCR_ADMIN_EXP_BASE] end,
  [IUWP2_OWN_INCR_LIMIT_BASE] = case substring(@bitmap,17,1) & 1 when 1 then @c129 else [IUWP2_OWN_INCR_LIMIT_BASE] end,
  [IUWP2_RI_RETN_BASE] = case substring(@bitmap,17,1) & 2 when 2 then @c130 else [IUWP2_RI_RETN_BASE] end,
  [IUWP2_UPR_AMT_OC_BASE] = case substring(@bitmap,17,1) & 4 when 4 then @c131 else [IUWP2_UPR_AMT_OC_BASE] end,
  [IUWP2_EPR_AMT_OC_BASE] = case substring(@bitmap,17,1) & 8 when 8 then @c132 else [IUWP2_EPR_AMT_OC_BASE] end,
  [IUWP2_DED_UPR_AMT_OC_BASE] = case substring(@bitmap,17,1) & 16 when 16 then @c133 else [IUWP2_DED_UPR_AMT_OC_BASE] end,
  [IUWP2_DED_EPR_AMT_OC_BASE] = case substring(@bitmap,17,1) & 32 when 32 then @c134 else [IUWP2_DED_EPR_AMT_OC_BASE] end,
  [IUWP2_AGREE_VAL_BASE] = case substring(@bitmap,17,1) & 64 when 64 then @c135 else [IUWP2_AGREE_VAL_BASE] end,
  [PLANINSMAP_ID] = case substring(@bitmap,17,1) & 128 when 128 then @c136 else [PLANINSMAP_ID] end,
  [IUWP2_ITEM_EFF_TM] = case substring(@bitmap,18,1) & 1 when 1 then @c137 else [IUWP2_ITEM_EFF_TM] end   where [IUWP2_POL_NO] = @pkc1
  and [IUWP2_POL_ENDT_NO] = @pkc2
  and [IUWP2_ITEM_NO] = @pkc3
  and [IUWP2_SECT_NO] = @pkc4
if @@rowcount = 0      if @@microsoftversion>0x07320000    Begin          set @primarykey_text = @primarykey_text + '[IUWP2_POL_NO] = ' + convert(nvarchar(100),@pkc1,1) + ', '     set @primarykey_text = @primarykey_text + '[IUWP2_POL_ENDT_NO] = ' + convert(nvarchar(100),@pkc2,1) + ', '     set @primarykey_text = @primarykey_text + '[IUWP2_ITEM_NO] = ' + convert(nvarchar(100),@pkc3,1) + ', '     set @primarykey_text = @primarykey_text + '[IUWP2_SECT_NO] = ' + convert(nvarchar(100),@pkc4,1)     exec sp_MSreplraiserror @errorid=20598, @param1=N'[FGEN_SG].[IUMPL2I]', @param2=@primarykey_text   End
end  
else  begin 
update [FGEN_SG].[IUMPL2I] set
  [IUWP2_ITEM_ST] = case substring(@bitmap,1,1) & 16 when 16 then @c5 else [IUWP2_ITEM_ST] end,
  [IUWP2_ENDT_CD] = case substring(@bitmap,1,1) & 32 when 32 then @c6 else [IUWP2_ENDT_CD] end,
  [IUWP2_ENDT_DC] = case substring(@bitmap,1,1) & 64 when 64 then @c7 else [IUWP2_ENDT_DC] end,
  [IUWP2_ITEM_EFF_DT] = case substring(@bitmap,1,1) & 128 when 128 then @c8 else [IUWP2_ITEM_EFF_DT] end,
  [IUWP2_ITEM_TO_DT] = case substring(@bitmap,2,1) & 1 when 1 then @c9 else [IUWP2_ITEM_TO_DT] end,
  [IUWP2_SECT_CL] = case substring(@bitmap,2,1) & 2 when 2 then @c10 else [IUWP2_SECT_CL] end,
  [IUWP2_TERM] = case substring(@bitmap,2,1) & 4 when 4 then @c11 else [IUWP2_TERM] end,
  [IUWP2_INT_CD] = case substring(@bitmap,2,1) & 8 when 8 then @c12 else [IUWP2_INT_CD] end,
  [IUWP2_INT_DC] = case substring(@bitmap,2,1) & 16 when 16 then @c13 else [IUWP2_INT_DC] end,
  [IUWP2_BAS_RT] = case substring(@bitmap,2,1) & 32 when 32 then @c14 else [IUWP2_BAS_RT] end,
  [IUWP2_POST_CD] = case substring(@bitmap,2,1) & 64 when 64 then @c15 else [IUWP2_POST_CD] end,
  [IUWP2_RSK_CAT] = case substring(@bitmap,2,1) & 128 when 128 then @c16 else [IUWP2_RSK_CAT] end,
  [IUWP2_RSK_BLK_CD] = case substring(@bitmap,3,1) & 1 when 1 then @c17 else [IUWP2_RSK_BLK_CD] end,
  [IUWP2_EML] = case substring(@bitmap,3,1) & 2 when 2 then @c18 else [IUWP2_EML] end,
  [IUWP2_CL_SCR_CD] = case substring(@bitmap,3,1) & 4 when 4 then @c19 else [IUWP2_CL_SCR_CD] end,
  [IUWP2_DEDUCT_TP] = case substring(@bitmap,3,1) & 8 when 8 then @c20 else [IUWP2_DEDUCT_TP] end,
  [IUWP2_DEDUCT] = case substring(@bitmap,3,1) & 16 when 16 then @c21 else [IUWP2_DEDUCT] end,
  [IUWP2_PROMPT1] = case substring(@bitmap,3,1) & 32 when 32 then @c22 else [IUWP2_PROMPT1] end,
  [IUWP2_PROMPT2] = case substring(@bitmap,3,1) & 64 when 64 then @c23 else [IUWP2_PROMPT2] end,
  [IUWP2_PROMPT3] = case substring(@bitmap,3,1) & 128 when 128 then @c24 else [IUWP2_PROMPT3] end,
  [IUWP2_DESC1] = case substring(@bitmap,4,1) & 1 when 1 then @c25 else [IUWP2_DESC1] end,
  [IUWP2_DESC2] = case substring(@bitmap,4,1) & 2 when 2 then @c26 else [IUWP2_DESC2] end,
  [IUWP2_DESC3] = case substring(@bitmap,4,1) & 4 when 4 then @c27 else [IUWP2_DESC3] end,
  [IUWP2_MAP_REF_NO] = case substring(@bitmap,4,1) & 8 when 8 then @c28 else [IUWP2_MAP_REF_NO] end,
  [IUWP2_DECLARATION_NO] = case substring(@bitmap,4,1) & 16 when 16 then @c29 else [IUWP2_DECLARATION_NO] end,
  [IUWP2_DECL_FOR] = case substring(@bitmap,4,1) & 32 when 32 then @c30 else [IUWP2_DECL_FOR] end,
  [IUWP2_INCR_SI] = case substring(@bitmap,4,1) & 64 when 64 then @c31 else [IUWP2_INCR_SI] end,
  [IUWP2_INCR_ADMIN_EXP] = case substring(@bitmap,4,1) & 128 when 128 then @c32 else [IUWP2_INCR_ADMIN_EXP] end,
  [IUWP2_INCR_ACT_PREM] = case substring(@bitmap,5,1) & 1 when 1 then @c33 else [IUWP2_INCR_ACT_PREM] end,
  [IUWP2_INCR_LIMIT] = case substring(@bitmap,5,1) & 2 when 2 then @c34 else [IUWP2_INCR_LIMIT] end,
  [IUWP2_INCR_UW_GPREM] = case substring(@bitmap,5,1) & 4 when 4 then @c35 else [IUWP2_INCR_UW_GPREM] end,
  [IUWP2_INCR_UW_NPREM] = case substring(@bitmap,5,1) & 8 when 8 then @c36 else [IUWP2_INCR_UW_NPREM] end,
  [IUWP2_INCR_AC_GPREM] = case substring(@bitmap,5,1) & 16 when 16 then @c37 else [IUWP2_INCR_AC_GPREM] end,
  [IUWP2_INCR_AC_NPREM] = case substring(@bitmap,5,1) & 32 when 32 then @c38 else [IUWP2_INCR_AC_NPREM] end,
  [IUWP2_OWN_INCR_SI] = case substring(@bitmap,5,1) & 64 when 64 then @c39 else [IUWP2_OWN_INCR_SI] end,
  [IUWP2_OWN_INCR_ADMIN_EXP] = case substring(@bitmap,5,1) & 128 when 128 then @c40 else [IUWP2_OWN_INCR_ADMIN_EXP] end,
  [IUWP2_OWN_INCR_ACT_PREM] = case substring(@bitmap,6,1) & 1 when 1 then @c41 else [IUWP2_OWN_INCR_ACT_PREM] end,
  [IUWP2_OWN_INCR_LIMIT] = case substring(@bitmap,6,1) & 2 when 2 then @c42 else [IUWP2_OWN_INCR_LIMIT] end,
  [IUWP2_OWN_INCR_UW_GPREM] = case substring(@bitmap,6,1) & 4 when 4 then @c43 else [IUWP2_OWN_INCR_UW_GPREM] end,
  [IUWP2_OWN_INCR_UW_NPREM] = case substring(@bitmap,6,1) & 8 when 8 then @c44 else [IUWP2_OWN_INCR_UW_NPREM] end,
  [IUWP2_OWN_INCR_AC_GPREM] = case substring(@bitmap,6,1) & 16 when 16 then @c45 else [IUWP2_OWN_INCR_AC_GPREM] end,
  [IUWP2_OWN_INCR_AC_NPREM] = case substring(@bitmap,6,1) & 32 when 32 then @c46 else [IUWP2_OWN_INCR_AC_NPREM] end,
  [IUWP2_RI_RETN] = case substring(@bitmap,6,1) & 64 when 64 then @c47 else [IUWP2_RI_RETN] end,
  [IUWP2_RETN_PER] = case substring(@bitmap,6,1) & 128 when 128 then @c48 else [IUWP2_RETN_PER] end,
  [IUWP2_WAR] = case substring(@bitmap,7,1) & 1 when 1 then @c49 else [IUWP2_WAR] end,
  [IUWP2_LAST_COVG_SEQ] = case substring(@bitmap,7,1) & 2 when 2 then @c50 else [IUWP2_LAST_COVG_SEQ] end,
  [IUWP2_MAX_SECT_NO] = case substring(@bitmap,7,1) & 4 when 4 then @c51 else [IUWP2_MAX_SECT_NO] end,
  [IUWP2_COVER_CD] = case substring(@bitmap,7,1) & 8 when 8 then @c52 else [IUWP2_COVER_CD] end,
  [IUWP2_COVER_CD_DC] = case substring(@bitmap,7,1) & 16 when 16 then @c53 else [IUWP2_COVER_CD_DC] end,
  [IUWP2_SH_TERM_LOADX] = case substring(@bitmap,7,1) & 32 when 32 then @c54 else [IUWP2_SH_TERM_LOADX] end,
  [IUWP2_SH_TERM_CANX] = case substring(@bitmap,7,1) & 64 when 64 then @c55 else [IUWP2_SH_TERM_CANX] end,
  [IUWP2_OTH_INT_PTY_CD] = case substring(@bitmap,7,1) & 128 when 128 then @c56 else [IUWP2_OTH_INT_PTY_CD] end,
  [IUWP2_OTH_INT_PTY] = case substring(@bitmap,8,1) & 1 when 1 then @c57 else [IUWP2_OTH_INT_PTY] end,
  [IUWP2_CATAST_CD] = case substring(@bitmap,8,1) & 2 when 2 then @c58 else [IUWP2_CATAST_CD] end,
  [IUWP2_EMLX] = case substring(@bitmap,8,1) & 4 when 4 then @c59 else [IUWP2_EMLX] end,
  [IUWP2_STAT_CD] = case substring(@bitmap,8,1) & 8 when 8 then @c60 else [IUWP2_STAT_CD] end,
  [IUWP2_NEW_PREM] = case substring(@bitmap,8,1) & 16 when 16 then @c61 else [IUWP2_NEW_PREM] end,
  [IUWP2_OWN_NEW_PREM] = case substring(@bitmap,8,1) & 32 when 32 then @c62 else [IUWP2_OWN_NEW_PREM] end,
  [IUWP2_CUM_SI] = case substring(@bitmap,8,1) & 64 when 64 then @c63 else [IUWP2_CUM_SI] end,
  [IUWP2_OWN_CUM_SI] = case substring(@bitmap,8,1) & 128 when 128 then @c64 else [IUWP2_OWN_CUM_SI] end,
  [ZS_TDAV1] = case substring(@bitmap,9,1) & 1 when 1 then @c65 else [ZS_TDAV1] end,
  [ZS_TDAV2] = case substring(@bitmap,9,1) & 2 when 2 then @c66 else [ZS_TDAV2] end,
  [IUWP2_SERV_ID] = case substring(@bitmap,9,1) & 4 when 4 then @c67 else [IUWP2_SERV_ID] end,
  [IUWP2_ITEM_SYN_KEY] = case substring(@bitmap,9,1) & 8 when 8 then @c68 else [IUWP2_ITEM_SYN_KEY] end,
  [IUWP2_UPR_AMT_OC] = case substring(@bitmap,9,1) & 16 when 16 then @c69 else [IUWP2_UPR_AMT_OC] end,
  [IUWP2_UPR_AMT_BASE] = case substring(@bitmap,9,1) & 32 when 32 then @c70 else [IUWP2_UPR_AMT_BASE] end,
  [IUWP2_EPR_AMT_OC] = case substring(@bitmap,9,1) & 64 when 64 then @c71 else [IUWP2_EPR_AMT_OC] end,
  [IUWP2_EPR_AMT_BASE] = case substring(@bitmap,9,1) & 128 when 128 then @c72 else [IUWP2_EPR_AMT_BASE] end,
  [IUWP2_DED_UPR_AMT_OC] = case substring(@bitmap,10,1) & 1 when 1 then @c73 else [IUWP2_DED_UPR_AMT_OC] end,
  [IUWP2_DED_UPR_AMT_BASE] = case substring(@bitmap,10,1) & 2 when 2 then @c74 else [IUWP2_DED_UPR_AMT_BASE] end,
  [IUWP2_DED_EPR_AMT_OC] = case substring(@bitmap,10,1) & 4 when 4 then @c75 else [IUWP2_DED_EPR_AMT_OC] end,
  [IUWP2_DED_EPR_AMT_BASE] = case substring(@bitmap,10,1) & 8 when 8 then @c76 else [IUWP2_DED_EPR_AMT_BASE] end,
  [IUWP2_UNLIMIT_SI] = case substring(@bitmap,10,1) & 16 when 16 then @c77 else [IUWP2_UNLIMIT_SI] end,
  [IUWP2_DED_CODE] = case substring(@bitmap,10,1) & 32 when 32 then @c78 else [IUWP2_DED_CODE] end,
  [IUWP2_PLAN_NO] = case substring(@bitmap,10,1) & 64 when 64 then @c79 else [IUWP2_PLAN_NO] end,
  [IUWP2_OWN_CHG_FLG] = case substring(@bitmap,10,1) & 128 when 128 then @c80 else [IUWP2_OWN_CHG_FLG] end,
  [IUWP2_CAR_CHG_FLG] = case substring(@bitmap,11,1) & 1 when 1 then @c81 else [IUWP2_CAR_CHG_FLG] end,
  [IUWP2_NCD_TRANSF] = case substring(@bitmap,11,1) & 2 when 2 then @c82 else [IUWP2_NCD_TRANSF] end,
  [IUWP2_PRORATA_BASIS] = case substring(@bitmap,11,1) & 4 when 4 then @c83 else [IUWP2_PRORATA_BASIS] end,
  [IUWP2_LAST_LOAD_REC] = case substring(@bitmap,11,1) & 8 when 8 then @c84 else [IUWP2_LAST_LOAD_REC] end,
  [IUWP2_INS_CD] = case substring(@bitmap,11,1) & 16 when 16 then @c85 else [IUWP2_INS_CD] end,
  [IUWP2_INS_NM] = case substring(@bitmap,11,1) & 32 when 32 then @c86 else [IUWP2_INS_NM] end,
  [IUWP2_ENDT_REAS] = case substring(@bitmap,11,1) & 64 when 64 then @c87 else [IUWP2_ENDT_REAS] end,
  [IUWP2_TERR_CD] = case substring(@bitmap,11,1) & 128 when 128 then @c88 else [IUWP2_TERR_CD] end,
  [IUWP2_ZIP_CD] = case substring(@bitmap,12,1) & 1 when 1 then @c89 else [IUWP2_ZIP_CD] end,
  [IUWP2_CON_CD] = case substring(@bitmap,12,1) & 2 when 2 then @c90 else [IUWP2_CON_CD] end,
  [IUWP2_UNIT] = case substring(@bitmap,12,1) & 4 when 4 then @c91 else [IUWP2_UNIT] end,
  [IUWP2_LOP] = case substring(@bitmap,12,1) & 8 when 8 then @c92 else [IUWP2_LOP] end,
  [IUWP2_SI_TP] = case substring(@bitmap,12,1) & 16 when 16 then @c93 else [IUWP2_SI_TP] end,
  [IUWP2_AGREE_VAL] = case substring(@bitmap,12,1) & 32 when 32 then @c94 else [IUWP2_AGREE_VAL] end,
  [IUWP2_SELF_INS_PER] = case substring(@bitmap,12,1) & 64 when 64 then @c95 else [IUWP2_SELF_INS_PER] end,
  [IUWP2_AD_REFUND_FLG] = case substring(@bitmap,12,1) & 128 when 128 then @c96 else [IUWP2_AD_REFUND_FLG] end,
  [IUWP2_FLAG1] = case substring(@bitmap,13,1) & 1 when 1 then @c97 else [IUWP2_FLAG1] end,
  [IUWP2_FLAG2] = case substring(@bitmap,13,1) & 2 when 2 then @c98 else [IUWP2_FLAG2] end,
  [IUWP2_FLAG3] = case substring(@bitmap,13,1) & 4 when 4 then @c99 else [IUWP2_FLAG3] end,
  [IUWP2_FLAG4] = case substring(@bitmap,13,1) & 8 when 8 then @c100 else [IUWP2_FLAG4] end,
  [IUWP2_FLAG5] = case substring(@bitmap,13,1) & 16 when 16 then @c101 else [IUWP2_FLAG5] end,
  [IUWP2_FLAG6] = case substring(@bitmap,13,1) & 32 when 32 then @c102 else [IUWP2_FLAG6] end,
  [IUWP2_FLAG7] = case substring(@bitmap,13,1) & 64 when 64 then @c103 else [IUWP2_FLAG7] end,
  [IUWP2_FLAG8] = case substring(@bitmap,13,1) & 128 when 128 then @c104 else [IUWP2_FLAG8] end,
  [CLASS_CODE] = case substring(@bitmap,14,1) & 1 when 1 then @c105 else [CLASS_CODE] end,
  [IUWP2_PREM_CURR] = case substring(@bitmap,14,1) & 2 when 2 then @c106 else [IUWP2_PREM_CURR] end,
  [IUWP2_PREM_CURR_RATE] = case substring(@bitmap,14,1) & 4 when 4 then @c107 else [IUWP2_PREM_CURR_RATE] end,
  [IUWP2_SI_CURR] = case substring(@bitmap,14,1) & 8 when 8 then @c108 else [IUWP2_SI_CURR] end,
  [IUWP2_SI_CURR_RATE] = case substring(@bitmap,14,1) & 16 when 16 then @c109 else [IUWP2_SI_CURR_RATE] end,
  [IUWP2_INCR_SI_BASE] = case substring(@bitmap,14,1) & 32 when 32 then @c110 else [IUWP2_INCR_SI_BASE] end,
  [IUWP2_OWN_INCR_SI_BASE] = case substring(@bitmap,14,1) & 64 when 64 then @c111 else [IUWP2_OWN_INCR_SI_BASE] end,
  [IUWP2_CUM_SI_BASE] = case substring(@bitmap,14,1) & 128 when 128 then @c112 else [IUWP2_CUM_SI_BASE] end,
  [IUWP2_OWN_CUM_SI_BASE] = case substring(@bitmap,15,1) & 1 when 1 then @c113 else [IUWP2_OWN_CUM_SI_BASE] end,
  [IUWP2_INCR_ACT_PREM_BASE] = case substring(@bitmap,15,1) & 2 when 2 then @c114 else [IUWP2_INCR_ACT_PREM_BASE] end,
  [IUWP2_INCR_UW_GPREM_BASE] = case substring(@bitmap,15,1) & 4 when 4 then @c115 else [IUWP2_INCR_UW_GPREM_BASE] end,
  [IUWP2_INCR_UW_NPREM_BASE] = case substring(@bitmap,15,1) & 8 when 8 then @c116 else [IUWP2_INCR_UW_NPREM_BASE] end,
  [IUWP2_INCR_AC_GPREM_BASE] = case substring(@bitmap,15,1) & 16 when 16 then @c117 else [IUWP2_INCR_AC_GPREM_BASE] end,
  [IUWP2_INCR_AC_NPREM_BASE] = case substring(@bitmap,15,1) & 32 when 32 then @c118 else [IUWP2_INCR_AC_NPREM_BASE] end,
  [IUWP2_OWN_INCR_ACT_PREM_BASE] = case substring(@bitmap,15,1) & 64 when 64 then @c119 else [IUWP2_OWN_INCR_ACT_PREM_BASE] end,
  [IUWP2_OWN_INCR_UW_GPREM_BASE] = case substring(@bitmap,15,1) & 128 when 128 then @c120 else [IUWP2_OWN_INCR_UW_GPREM_BASE] end,
  [IUWP2_OWN_INCR_UW_NPREM_BASE] = case substring(@bitmap,16,1) & 1 when 1 then @c121 else [IUWP2_OWN_INCR_UW_NPREM_BASE] end,
  [IUWP2_OWN_INCR_AC_GPREM_BASE] = case substring(@bitmap,16,1) & 2 when 2 then @c122 else [IUWP2_OWN_INCR_AC_GPREM_BASE] end,
  [IUWP2_OWN_INCR_AC_NPREM_BASE] = case substring(@bitmap,16,1) & 4 when 4 then @c123 else [IUWP2_OWN_INCR_AC_NPREM_BASE] end,
  [IUWP2_NEW_PREM_BASE] = case substring(@bitmap,16,1) & 8 when 8 then @c124 else [IUWP2_NEW_PREM_BASE] end,
  [IUWP2_OWN_NEW_PREM_BASE] = case substring(@bitmap,16,1) & 16 when 16 then @c125 else [IUWP2_OWN_NEW_PREM_BASE] end,
  [IUWP2_INCR_ADMIN_EXP_BASE] = case substring(@bitmap,16,1) & 32 when 32 then @c126 else [IUWP2_INCR_ADMIN_EXP_BASE] end,
  [IUWP2_INCR_LIMIT_BASE] = case substring(@bitmap,16,1) & 64 when 64 then @c127 else [IUWP2_INCR_LIMIT_BASE] end,
  [IUWP2_OWN_INCR_ADMIN_EXP_BASE] = case substring(@bitmap,16,1) & 128 when 128 then @c128 else [IUWP2_OWN_INCR_ADMIN_EXP_BASE] end,
  [IUWP2_OWN_INCR_LIMIT_BASE] = case substring(@bitmap,17,1) & 1 when 1 then @c129 else [IUWP2_OWN_INCR_LIMIT_BASE] end,
  [IUWP2_RI_RETN_BASE] = case substring(@bitmap,17,1) & 2 when 2 then @c130 else [IUWP2_RI_RETN_BASE] end,
  [IUWP2_UPR_AMT_OC_BASE] = case substring(@bitmap,17,1) & 4 when 4 then @c131 else [IUWP2_UPR_AMT_OC_BASE] end,
  [IUWP2_EPR_AMT_OC_BASE] = case substring(@bitmap,17,1) & 8 when 8 then @c132 else [IUWP2_EPR_AMT_OC_BASE] end,
  [IUWP2_DED_UPR_AMT_OC_BASE] = case substring(@bitmap,17,1) & 16 when 16 then @c133 else [IUWP2_DED_UPR_AMT_OC_BASE] end,
  [IUWP2_DED_EPR_AMT_OC_BASE] = case substring(@bitmap,17,1) & 32 when 32 then @c134 else [IUWP2_DED_EPR_AMT_OC_BASE] end,
  [IUWP2_AGREE_VAL_BASE] = case substring(@bitmap,17,1) & 64 when 64 then @c135 else [IUWP2_AGREE_VAL_BASE] end,
  [PLANINSMAP_ID] = case substring(@bitmap,17,1) & 128 when 128 then @c136 else [PLANINSMAP_ID] end,
  [IUWP2_ITEM_EFF_TM] = case substring(@bitmap,18,1) & 1 when 1 then @c137 else [IUWP2_ITEM_EFF_TM] end   where [IUWP2_POL_NO] = @pkc1
  and [IUWP2_POL_ENDT_NO] = @pkc2
  and [IUWP2_ITEM_NO] = @pkc3
  and [IUWP2_SECT_NO] = @pkc4
if @@rowcount = 0      if @@microsoftversion>0x07320000    Begin          set @primarykey_text = @primarykey_text + '[IUWP2_POL_NO] = ' + convert(nvarchar(100),@pkc1,1) + ', '     set @primarykey_text = @primarykey_text + '[IUWP2_POL_ENDT_NO] = ' + convert(nvarchar(100),@pkc2,1) + ', '     set @primarykey_text = @primarykey_text + '[IUWP2_ITEM_NO] = ' + convert(nvarchar(100),@pkc3,1) + ', '     set @primarykey_text = @primarykey_text + '[IUWP2_SECT_NO] = ' + convert(nvarchar(100),@pkc4,1)     exec sp_MSreplraiserror @errorid=20598, @param1=N'[FGEN_SG].[IUMPL2I]', @param2=@primarykey_text   End
end 
end 
