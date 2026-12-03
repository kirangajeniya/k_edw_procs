-- Database: dbmonitor
-- Schema: dbo
-- Procedure: sp_MSins_dboIAXMCVCD

create procedure [sp_MSins_dboIAXMCVCD]
    @c1 varchar(6),
    @c2 varchar(100),
    @c3 varchar(2),
    @c4 varchar(1),
    @c5 varchar(4),
    @c6 varchar(1),
    @c7 varchar(8),
    @c8 varchar(1),
    @c9 varchar(1),
    @c10 varchar(1),
    @c11 varchar(1),
    @c12 varchar(6),
    @c13 numeric(15,2),
    @c14 numeric(11,8),
    @c15 varchar(6),
    @c16 varchar(1),
    @c17 varchar(1),
    @c18 varchar(1),
    @c19 varchar(2),
    @c20 numeric(15,2),
    @c21 numeric(11,8),
    @c22 varchar(6),
    @c23 varchar(1),
    @c24 varchar(1),
    @c25 varchar(1),
    @c26 varchar(2),
    @c27 varchar(8),
    @c28 varchar(1),
    @c29 varchar(2),
    @c30 varchar(30),
    @c31 varchar(8),
    @c32 varchar(8),
    @c33 numeric(6,0),
    @c34 numeric(6,0),
    @c35 varchar(1),
    @c36 varchar(3),
    @c37 varchar(8),
    @c38 varchar(8),
    @c39 numeric(6,0),
    @c40 numeric(6,0),
    @c41 varchar(1),
    @c42 varchar(3),
    @c43 varchar(8),
    @c44 varchar(8),
    @c45 numeric(6,0),
    @c46 numeric(6,0),
    @c47 varchar(1),
    @c48 numeric(12,0),
    @c49 numeric(6,0),
    @c50 numeric(6,0),
    @c51 varchar(1),
    @c52 varchar(2),
    @c53 numeric(11,8),
    @c54 varchar(2),
    @c55 varchar(6),
    @c56 varchar(2),
    @c57 varchar(1),
    @c58 numeric(14,2),
    @c59 varchar(1),
    @c60 varchar(1),
    @c61 varchar(1),
    @c62 varchar(1),
    @c63 numeric(10,7),
    @c64 varchar(6),
    @c65 varchar(1),
    @c66 varchar(1),
    @c67 varchar(2),
    @c68 varchar(10),
    @c69 varchar(4),
    @c70 varchar(4),
    @c71 varchar(1),
    @c72 varchar(5),
    @c73 varchar(2000),
    @c74 varchar(2000),
    @c75 varchar(60),
    @c76 char(1),
    @c77 char(1),
    @c78 char(1),
    @c79 varchar(1)
as
begin  
 insert into [FGEN_SG].[IAXMCVCD] (
  [IAXCV_CD],
  [IAXCV_DC],
  [IAXCV_CAT],
  [IAXCV_CD_TP],
  [IAXCV_CUR],
  [IAXCV_IN_EX_IND],
  [IAXCV_NM_CD],
  [IAXCV_INST_IND],
  [IAXCV_CR_DR_IND],
  [IAXCV_N_G_IND],
  [IAXCV_DISC_TP],
  [IAXCV_COMM_PNL_TAB],
  [IAXCV_ACT_AMT],
  [IAXCV_ACT_PERC],
  [IAXCV_ACT_LGC],
  [IAXCV_ACT_RT_CAL],
  [IAXCV_ACT_CAL_OVR],
  [IAXCV_ACT_RND_TP],
  [IAXCV_ACT_RND_NR_UNIT],
  [IAXCV_NOT_AMT],
  [IAXCV_NOT_PERC],
  [IAXCV_NOT_LGC],
  [IAXCV_NOT_RT_CAL],
  [IAXCV_NOT_CAL_OVR],
  [IAXCV_NOT_RND_TP],
  [IAXCV_NOT_RND_NR_UNT],
  [IAXCV_GPCD],
  [IAXCV_FAC_COMP_IND],
  [IAXCV_WEIGHT],
  [IAXCV_ENT_ID],
  [IAXCV_ENT_TRM_ID],
  [IAXCV_ENT_FNC_ID],
  [IAXCV_ENT_DT],
  [IAXCV_ENT_TM],
  [IAXCV_ENT_MOD],
  [IAXCV_AUT_ID1],
  [IAXCV_AUT_TRM1],
  [IAXCV_AUT_FNC1],
  [IAXCV_AUT_DT1],
  [IAXCV_AUT_TM1],
  [IAXCV_AUT_MOD1],
  [IAXCV_AUT_ID2],
  [IAXCV_AUT_TRM2],
  [IAXCV_AUT_FNC2],
  [IAXCV_AUT_DT2],
  [IAXCV_AUT_TM2],
  [IAXCV_AUT_MOD2],
  [IAXCV_TRANS_ID],
  [IAXCV_EFF_DT],
  [IAXCV_EFF_TM],
  [IAXCV_ADJ_FLG],
  [IAXCV_SUBCAT],
  [IAXCV_ADJ_PER],
  [IAXCV_CAL_BASIS],
  [IAXCV_OTH_COVG],
  [IAXCV_RND_TO_PL],
  [IAXCV_RND_TP],
  [IAXCV_MIN_PREM],
  [IAXCV_PIAM_TP],
  [IAXCV_GST_TP],
  [IAXCV_LEVEL],
  [IAXCV_SI_BASIS_TP],
  [IAXCV_SI_BASIS_PER],
  [IAXCV_SI_BASIS_COVG],
  [IAXCV_REG_NO],
  [IAXCV_RI_COVG_IND],
  [IAXCV_RI_BENEFIT_GP],
  [ZS_SDAV],
  [IAXCV_SI_LABEL],
  [IAXCV_LIMIT_LABEL],
  [DEFUNCT],
  [HASALLOW],
  [GRP_LIST],
  [PROD_LIST],
  [IAXCV_DC2],
  [IAXCV_FGH_ACTIVE_FLAG],
  [IAXCV_FGH_REINSTMT_FLAG],
  [IAXCV_FGH_HEALTH_FLAG],
  [IAXCV_COINS_RCVR_IND]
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
  @c79 ) 
end  
