-- Database: dbmonitor
-- Schema: dbo
-- Procedure: sp_MSins_dboIAXMCLCD

create procedure [sp_MSins_dboIAXMCLCD]
    @c1 varchar(4),
    @c2 varchar(60),
    @c3 varchar(1),
    @c4 varchar(4),
    @c5 varchar(4),
    @c6 varchar(4),
    @c7 varchar(4),
    @c8 varchar(4),
    @c9 varchar(4),
    @c10 varchar(1),
    @c11 varchar(4),
    @c12 varchar(4),
    @c13 varchar(8),
    @c14 varchar(4),
    @c15 varchar(4),
    @c16 varchar(1),
    @c17 varchar(1),
    @c18 varchar(30),
    @c19 varchar(8),
    @c20 varchar(8),
    @c21 numeric(6,0),
    @c22 numeric(6,0),
    @c23 varchar(1),
    @c24 varchar(3),
    @c25 varchar(8),
    @c26 varchar(8),
    @c27 numeric(6,0),
    @c28 numeric(6,0),
    @c29 varchar(1),
    @c30 varchar(3),
    @c31 varchar(8),
    @c32 varchar(8),
    @c33 numeric(6,0),
    @c34 numeric(6,0),
    @c35 varchar(1),
    @c36 numeric(12,0),
    @c37 numeric(6,0),
    @c38 numeric(6,0),
    @c39 varchar(10),
    @c40 varchar(10),
    @c41 varchar(10),
    @c42 varchar(6),
    @c43 numeric(12,8),
    @c44 numeric(12,8),
    @c45 numeric(12,8),
    @c46 numeric(12,8),
    @c47 numeric(12,8),
    @c48 numeric(12,8),
    @c49 numeric(12,8),
    @c50 numeric(12,8),
    @c51 numeric(12,8),
    @c52 numeric(4,0),
    @c53 numeric(4,0),
    @c54 numeric(4,0),
    @c55 numeric(4,0),
    @c56 numeric(4,0),
    @c57 numeric(4,0),
    @c58 numeric(4,0),
    @c59 numeric(4,0),
    @c60 numeric(4,0),
    @c61 varchar(1),
    @c62 varchar(1),
    @c63 varchar(4),
    @c64 varchar(2),
    @c65 varchar(1),
    @c66 varchar(15),
    @c67 varchar(10),
    @c68 varchar(30),
    @c69 varchar(30),
    @c70 varchar(5),
    @c71 varchar(1),
    @c72 varchar(2000),
    @c73 varchar(2000)
as
begin  
 insert into [FGEN_SG].[IAXMCLCD] (
  [IAXCL_CD],
  [IAXCL_DC],
  [IAXCL_SCR_CD],
  [IAXCL_RSK_CAT],
  [IAXCL_VEH_CL],
  [IAXCL_COV_TP],
  [IAXCL_USG_CD],
  [IAXCL_OCCUP_CAT],
  [IAXCL_MAR_STS],
  [IAXCL_SEX],
  [IAXCL_SCL_BEN],
  [IAXCL_BLD_TP],
  [IAXCL_OCCUP_CD],
  [IAXCL_INT_CD],
  [IAXCL_SHIP_CL],
  [IAXCL_366_DAYS_FLAG],
  [IAXCL_COV_SCR_TP],
  [IAXCL_ENT_ID],
  [IAXCL_ENT_TRM_ID],
  [IAXCL_ENT_FNC_ID],
  [IAXCL_ENT_DT],
  [IAXCL_ENT_TM],
  [IAXCL_ENT_MOD],
  [IAXCL_AUT_ID1],
  [IAXCL_AUT_TRM1],
  [IAXCL_AUT_FNC1],
  [IAXCL_AUT_DT1],
  [IAXCL_AUT_TM1],
  [IAXCL_AUT_MOD1],
  [IAXCL_AUT_ID2],
  [IAXCL_AUT_TRM2],
  [IAXCL_AUT_FNC2],
  [IAXCL_AUT_DT2],
  [IAXCL_AUT_TM2],
  [IAXCL_AUT_MOD2],
  [IAXCL_TRANS_ID],
  [IAXCL_EFF_DT],
  [IAXCL_EFF_TM],
  [IAXCL_PROMPT1],
  [IAXCL_PROMPT2],
  [IAXCL_PROMPT3],
  [IAXCL_NCD_COV],
  [IAXCL_NCD_PER_TABL1],
  [IAXCL_NCD_PER_TABL2],
  [IAXCL_NCD_PER_TABL3],
  [IAXCL_NCD_PER_TABL4],
  [IAXCL_NCD_PER_TABL5],
  [IAXCL_NCD_PER_TABL6],
  [IAXCL_NCD_PER_TABL7],
  [IAXCL_NCD_PER_TABL8],
  [IAXCL_NCD_PER_TABL9],
  [IAXCL_NCD_CLM_YR_TABL1],
  [IAXCL_NCD_CLM_YR_TABL2],
  [IAXCL_NCD_CLM_YR_TABL3],
  [IAXCL_NCD_CLM_YR_TABL4],
  [IAXCL_NCD_CLM_YR_TABL5],
  [IAXCL_NCD_CLM_YR_TABL6],
  [IAXCL_NCD_CLM_YR_TABL7],
  [IAXCL_NCD_CLM_YR_TABL8],
  [IAXCL_NCD_CLM_YR_TABL9],
  [IAXCL_BLK_TYPE],
  [IAXCL_PIAM_TP],
  [IAXCL_OTH_CLS],
  [IAXCL_HK_MT],
  [IAXCL_HK_MC],
  [IAXCL_M_CLS_CD],
  [ZS_SDAV],
  [IAXCL_RISK_TAB],
  [IAXCL_COVG_TAB],
  [HASALLOW],
  [DEFUNCT],
  [GRP_LIST],
  [PROD_LIST]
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
  @c73 ) 
end  
