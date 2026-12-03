-- Database: dbmonitor
-- Schema: dbo
-- Procedure: sp_MSins_dboIUMPL4P

create procedure [sp_MSins_dboIUMPL4P]
    @c1 varchar(16),
    @c2 varchar(3),
    @c3 varchar(6),
    @c4 numeric(2,0),
    @c5 numeric(21,6),
    @c6 numeric(21,6),
    @c7 numeric(21,6),
    @c8 numeric(21,6),
    @c9 varchar(2),
    @c10 float,
    @c11 numeric(12,8),
    @c12 varchar(20),
    @c13 varchar(2),
    @c14 varchar(2),
    @c15 varchar(1),
    @c16 varchar(1),
    @c17 varchar(4),
    @c18 numeric(12,6),
    @c19 varchar(1),
    @c20 varchar(12),
    @c21 varchar(1),
    @c22 varchar(1),
    @c23 numeric(21,6),
    @c24 numeric(21,6),
    @c25 numeric(21,6),
    @c26 numeric(21,6),
    @c27 numeric(21,6),
    @c28 numeric(21,6),
    @c29 numeric(21,6),
    @c30 numeric(21,6),
    @c31 numeric(21,6),
    @c32 numeric(21,6),
    @c33 numeric(21,6),
    @c34 numeric(21,6),
    @c35 varchar(1),
    @c36 numeric(12,8),
    @c37 numeric(12,8),
    @c38 numeric(12,8),
    @c39 varchar(4),
    @c40 numeric(12,6),
    @c41 varchar(4),
    @c42 numeric(12,6),
    @c43 numeric(21,6),
    @c44 numeric(21,6),
    @c45 numeric(21,6),
    @c46 numeric(21,6),
    @c47 numeric(21,6),
    @c48 numeric(21,6),
    @c49 numeric(21,6),
    @c50 numeric(21,6),
    @c51 numeric(21,6),
    @c52 numeric(21,6),
    @c53 numeric(21,6),
    @c54 numeric(21,6),
    @c55 numeric(21,6),
    @c56 numeric(21,6),
    @c57 numeric(21,6),
    @c58 numeric(21,6)
as
begin  
 insert into [FGEN_SG].[IUMPL4P] (
  [IUWP4_POL_NO],
  [IUWP4_POL_ENDT_NO],
  [IUWP4_COVG_CD],
  [IUWP4_COVG_SEQ],
  [IUWP4_OLD_CUM_PREM],
  [IUWP4_NEW_INCR_PREM],
  [IUWP4_OWN_NEW_INCR_PREM],
  [IUWP4_BASIS_AMT],
  [IUWP4_RT_TYPE],
  [IUWP4_RT_U],
  [IUWP4_RT_S],
  [IUWP4_RT_TXT],
  [IUWP4_COVG_CAT],
  [IUWP4_COVG_SUBCAT],
  [IUWP4_COVG_DRCR_IND],
  [IUWP4_COVG_OVR_FLG],
  [IUWP4_COVG_CUR_CD],
  [IUWP4_COVG_CUR_HM_RT],
  [IUWP4_COVG_RECALC_FLG],
  [IUWP4_NM_CD],
  [IUWP4_FIRST_TIME],
  [IUWP4_IN_EX_IND],
  [IUWP4_AMT_U],
  [IUWP4_AMT_S],
  [IUWP4_OLD_ANNUAL_PRM],
  [IUWP4_OWN_OLD_ANNUAL_PRM],
  [IUWP4_NEW_ANNUAL_PRM],
  [IUWP4_OWN_NEW_ANNUAL_PRM],
  [IUWP4_NEW_PRORATA_PRM],
  [IUWP4_OWN_NEW_PRORATA_PRM],
  [IUWP4_OLD_MODAL_PRM],
  [IUWP4_OWN_OLD_MODAL_PRM],
  [IUWP4_NEW_MODAL_PRM],
  [IUWP4_OWN_NEW_MODAL_PRM],
  [IUWP4_RATE_VERS_FLG],
  [IUWP4_PRORATA_FULL],
  [IUWP4_PRORATA_EXP],
  [IUWP4_PRORATA_UNEXP],
  [IUWP4_PREM_CURR],
  [IUWP4_PREM_CURR_RATE],
  [IUWP4_SI_CURR],
  [IUWP4_SI_CURR_RATE],
  [IUWP4_OLD_CUM_PREM_BASE],
  [IUWP4_NEW_INCR_PREM_BASE],
  [IUWP4_OWN_NEW_INCR_PREM_BASE],
  [IUWP4_OLD_ANNUAL_PRM_BASE],
  [IUWP4_OWN_OLD_ANNUAL_PRM_BASE],
  [IUWP4_NEW_ANNUAL_PRM_BASE],
  [IUWP4_OWN_NEW_ANNUAL_PRM_BASE],
  [IUWP4_NEW_PRORATA_PRM_BASE],
  [IUWP4_OWN_NEW_PRORATA_PRM_BASE],
  [IUWP4_OLD_MODAL_PRM_BASE],
  [IUWP4_OWN_OLD_MODAL_PRM_BASE],
  [IUWP4_NEW_MODAL_PRM_BASE],
  [IUWP4_OWN_NEW_MODAL_PRM_BASE],
  [IUWP4_BASIS_AMT_BASE],
  [IUWP4_AMT_U_BASE],
  [IUWP4_AMT_S_BASE]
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
  @c58 ) 
end  
