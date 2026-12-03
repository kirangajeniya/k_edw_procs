-- Database: dbmonitor
-- Schema: dbo
-- Procedure: sp_MSins_dboIUMPL3

create procedure [sp_MSins_dboIUMPL3]
    @c1 varchar(16),
    @c2 varchar(3),
    @c3 varchar(5),
    @c4 varchar(2),
    @c5 varchar(6),
    @c6 numeric(5,0),
    @c7 numeric(21,6),
    @c8 numeric(21,6),
    @c9 numeric(21,6),
    @c10 numeric(21,6),
    @c11 numeric(21,6),
    @c12 numeric(21,6),
    @c13 float,
    @c14 numeric(13,8),
    @c15 numeric(13,8),
    @c16 numeric(13,8),
    @c17 numeric(21,6),
    @c18 numeric(21,6),
    @c19 varchar(300),
    @c20 numeric(21,6),
    @c21 numeric(21,6),
    @c22 varchar(2),
    @c23 numeric(21,6),
    @c24 numeric(21,6),
    @c25 varchar(1),
    @c26 varchar(1),
    @c27 varchar(1),
    @c28 numeric(15,0),
    @c29 varchar(30),
    @c30 varchar(2),
    @c31 varchar(2),
    @c32 varchar(1),
    @c33 varchar(12),
    @c34 numeric(13,8),
    @c35 numeric(13,8),
    @c36 numeric(12,8),
    @c37 varchar(1),
    @c38 varchar(1),
    @c39 numeric(21,6),
    @c40 numeric(21,6),
    @c41 varchar(4),
    @c42 numeric(21,6),
    @c43 varchar(1),
    @c44 varchar(4),
    @c45 numeric(21,6),
    @c46 numeric(21,6),
    @c47 numeric(21,6),
    @c48 numeric(21,6),
    @c49 numeric(21,6),
    @c50 numeric(21,6),
    @c51 numeric(1,0),
    @c52 numeric(1,0),
    @c53 numeric(1,0),
    @c54 varchar(1),
    @c55 numeric(21,6),
    @c56 numeric(7,4),
    @c57 varchar(4),
    @c58 varchar(1),
    @c59 varchar(4),
    @c60 numeric(12,6),
    @c61 varchar(4),
    @c62 numeric(12,6),
    @c63 numeric(21,6),
    @c64 numeric(21,6),
    @c65 numeric(21,6),
    @c66 numeric(21,6),
    @c67 numeric(21,6),
    @c68 numeric(21,6),
    @c69 numeric(21,6),
    @c70 numeric(21,6),
    @c71 numeric(21,6),
    @c72 numeric(21,6),
    @c73 numeric(21,6),
    @c74 numeric(21,6),
    @c75 numeric(21,6),
    @c76 numeric(21,6),
    @c77 numeric(21,6),
    @c78 numeric(21,6),
    @c79 numeric(21,6),
    @c80 numeric(21,6),
    @c81 numeric(6,0),
    @c82 varchar(4),
    @c83 numeric(21,6),
    @c84 varchar(4),
    @c85 varchar(4),
    @c86 numeric(21,6),
    @c87 varchar(10),
    @c88 numeric(21,6),
    @c89 varchar(10),
    @c90 numeric(21,6),
    @c91 numeric(21,6)
as
begin  
 insert into [FGEN_SG].[IUMPL3] (
  [IUWP3_POL_NO],
  [IUWP3_POL_ENDT_NO],
  [IUWP3_ITEM_NO],
  [IUWP3_SECT_NO],
  [IUWP3_COVG_CD],
  [IUWP3_COVG_SEQ],
  [IUWP3_OLD_CUM_SI],
  [IUWP3_OLD_CUM_PREM],
  [IUWP3_INCR_SI],
  [IUWP3_OWN_INCR_SI],
  [IUWP3_INCR_PREM],
  [IUWP3_OWN_INCR_PREM],
  [IUWP3_RT_U],
  [IUWP3_RT_S],
  [IUWP3_LOAD_U],
  [IUWP3_LOAD_S],
  [IUWP3_AMT_U],
  [IUWP3_AMT_S],
  [IUWP3_RT_TXT],
  [IUWP3_BASIS],
  [IUWP3_PRM_UNEXP],
  [IUWP3_RT_TYPE],
  [IUWP3_NEW_PREM_U],
  [IUWP3_NEW_PREM_S],
  [IUWP3_RECALC_FLG],
  [IUWP3_OVR_FLG],
  [IUWP3_DEDUCTIBLE_TYPE],
  [IUWP3_DEDUCTIBLE_AMT],
  [IUWP3_REASON],
  [IUWP3_CAT],
  [IUWP3_SUBCAT],
  [IUWP3_DRCR_IND],
  [IUWP3_NM_CD],
  [IUWP3_FINAL_RT_U],
  [IUWP3_FINAL_RT_S],
  [IUWP3_COVG_LOAD_S],
  [IUWP3_FIRST_TIME],
  [IUWP3_IN_EX_IND],
  [IUWP3_OWN_NEW_PREM_U],
  [IUWP3_OWN_NEW_PREM_S],
  [IUWP3_CATAST_ZONE],
  [IUWP3_LIMIT],
  [IUWP3_UNLIMIT_SI],
  [IUWP3_DED_CODE],
  [IUWP3_OLD_ANNUAL_PRM],
  [IUWP3_OWN_OLD_ANNUAL_PRM],
  [IUWP3_OLD_MODAL_PRM],
  [IUWP3_OWN_OLD_MODAL_PRM],
  [IUWP3_NEW_MODAL_PRM],
  [IUWP3_OWN_NEW_MODAL_PRM],
  [IUWP3_RATE_VERS_FLG],
  [IUWP3_LAST_LOAD_REC],
  [IUWP3_UNIT],
  [IUWP3_SI_TP],
  [IUWP3_AGREE_VAL],
  [IUWP3_SELF_INS_PERC],
  [IUWP3_LOAD_FLG],
  [IUWP3_IDV_FLG],
  [IUWP3_PREM_CURR],
  [IUWP3_PREM_CURR_RATE],
  [IUWP3_SI_CURR],
  [IUWP3_SI_CURR_RATE],
  [IUWP3_OLD_CUM_SI_BASE],
  [IUWP3_INCR_SI_BASE],
  [IUWP3_OWN_INCR_SI_BASE],
  [IUWP3_OLD_CUM_PREM_BASE],
  [IUWP3_INCR_PREM_BASE],
  [IUWP3_OWN_INCR_PREM_BASE],
  [IUWP3_NEW_PREM_U_BASE],
  [IUWP3_NEW_PREM_S_BASE],
  [IUWP3_OLD_ANNUAL_PRM_BASE],
  [IUWP3_OWN_OLD_ANNUAL_PRM_BASE],
  [IUWP3_OLD_MODAL_PRM_BASE],
  [IUWP3_OWN_OLD_MODAL_PRM_BASE],
  [IUWP3_NEW_MODAL_PRM_BASE],
  [IUWP3_OWN_NEW_MODAL_PRM_BASE],
  [IUWP3_PRM_UNEXP_BASE],
  [IUWP3_AMT_U_BASE],
  [IUWP3_AMT_S_BASE],
  [IUWP3_AGREE_VAL_BASE],
  [IUWP3_EFF_DATE],
  [IUWP3_EXCESS_CODE],
  [IUWP3_EXCESS_AMT],
  [IUWFGH_PLN_CD],
  [IUWFGH_COB_CD],
  [IUWFGH_BENF_LMT1],
  [IUWFGH_BENF_LMT1_TYPE],
  [IUWFGH_BENF_LMT2],
  [IUWFGH_BENF_LMT2_TYPE],
  [IUWFGH_CO_PYMT],
  [IUWFGH_DEDUCTIBLES]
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
  @c91 ) 
end  
